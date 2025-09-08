#!/bin/bash

# Self-Signed Certificate Generation Script
# This script generates a self-signed TLS certificate for Boundary

set -e  # Exit on any error

# Default values
CERT_NAME="boundary"
DOMAIN="boundary.local"
OUTPUT_DIR="./certs"
KEY_SIZE="2048"
VALIDITY_DAYS="365"
COUNTRY="US"
STATE="California"
CITY="San Francisco"
ORG="Boundary POV"
OU="IT Department"
EMAIL="admin@boundary.local"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to show usage
show_usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  -n, --name NAME        Certificate name (default: $CERT_NAME)"
    echo "  -d, --domain DOMAIN    Domain name (default: $DOMAIN)"
    echo "  -o, --output DIR       Output directory (default: $OUTPUT_DIR)"
    echo "  -s, --size SIZE        Key size (default: $KEY_SIZE)"
    echo "  -v, --validity DAYS    Validity in days (default: $VALIDITY_DAYS)"
    echo "  -c, --country CODE     Country code (default: $COUNTRY)"
    echo "  --state STATE          State/Province (default: $STATE)"
    echo "  --city CITY            City (default: $CITY)"
    echo "  --org ORG              Organization (default: $ORG)"
    echo "  --ou OU                Organizational Unit (default: $OU)"
    echo "  --email EMAIL          Email address (default: $EMAIL)"
    echo "  -h, --help             Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0                                              # Generate default certificate"
    echo "  $0 -d boundary.example.com -v 730              # Custom domain, 2 years validity"
    echo "  $0 -n azure-boundary --org \"My Company\"        # Custom name and organization"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -n|--name)
            CERT_NAME="$2"
            shift 2
            ;;
        -d|--domain)
            DOMAIN="$2"
            shift 2
            ;;
        -o|--output)
            OUTPUT_DIR="$2"
            shift 2
            ;;
        -s|--size)
            KEY_SIZE="$2"
            shift 2
            ;;
        -v|--validity)
            VALIDITY_DAYS="$2"
            shift 2
            ;;
        -c|--country)
            COUNTRY="$2"
            shift 2
            ;;
        --state)
            STATE="$2"
            shift 2
            ;;
        --city)
            CITY="$2"
            shift 2
            ;;
        --org)
            ORG="$2"
            shift 2
            ;;
        --ou)
            OU="$2"
            shift 2
            ;;
        --email)
            EMAIL="$2"
            shift 2
            ;;
        -h|--help)
            show_usage
            exit 0
            ;;
        *)
            print_error "Unknown option: $1"
            show_usage
            exit 1
            ;;
    esac
done

# Validate key size
if [[ "$KEY_SIZE" -lt 1024 ]]; then
    print_error "Key size must be at least 1024 bits"
    exit 1
fi

# Create output directory if it doesn't exist
if [[ ! -d "$OUTPUT_DIR" ]]; then
    print_info "Creating directory: $OUTPUT_DIR"
    mkdir -p "$OUTPUT_DIR"
fi

# Set file paths
PRIVATE_KEY="$OUTPUT_DIR/$CERT_NAME.key"
CERTIFICATE="$OUTPUT_DIR/$CERT_NAME.crt"
CSR_FILE="$OUTPUT_DIR/$CERT_NAME.csr"
CONFIG_FILE="$OUTPUT_DIR/$CERT_NAME.conf"
CA_BUNDLE="$OUTPUT_DIR/ca-bundle.crt"

# Check if certificate already exists
if [[ -f "$CERTIFICATE" ]]; then
    print_warning "Certificate already exists: $CERTIFICATE"
    read -p "Do you want to overwrite it? (y/N): " -r
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "Certificate generation cancelled"
        exit 0
    fi
fi

# Create OpenSSL configuration file
print_info "Creating OpenSSL configuration..."
cat > "$CONFIG_FILE" << EOF
[req]
default_bits = $KEY_SIZE
prompt = no
distinguished_name = req_distinguished_name
req_extensions = v3_req
x509_extensions = v3_ca

[req_distinguished_name]
C = $COUNTRY
ST = $STATE
L = $CITY
O = $ORG
OU = $OU
CN = $DOMAIN
emailAddress = $EMAIL

[v3_req]
basicConstraints = CA:FALSE
keyUsage = nonRepudiation, digitalSignature, keyEncipherment
subjectAltName = @alt_names

[v3_ca]
basicConstraints = critical,CA:true
keyUsage = critical, digitalSignature, keyEncipherment, keyCertSign
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid:always,issuer:always
subjectAltName = @alt_names

[alt_names]
DNS.1 = $DOMAIN
DNS.2 = localhost
DNS.3 = *.${DOMAIN#*.}
IP.1 = 127.0.0.1
IP.2 = ::1
EOF

print_info "Generating certificate..."
print_info "Domain: $DOMAIN"
print_info "Key size: $KEY_SIZE bits"
print_info "Validity: $VALIDITY_DAYS days"
print_info "Output directory: $OUTPUT_DIR"

# Generate private key
print_info "Generating private key..."
openssl genrsa -out "$PRIVATE_KEY" "$KEY_SIZE"

# Generate certificate signing request (CSR)
print_info "Generating certificate signing request..."
openssl req -new -key "$PRIVATE_KEY" -out "$CSR_FILE" -config "$CONFIG_FILE"

# Generate self-signed certificate
print_info "Generating self-signed certificate..."
openssl x509 -req -in "$CSR_FILE" -signkey "$PRIVATE_KEY" -out "$CERTIFICATE" \
    -days "$VALIDITY_DAYS" -extensions v3_req -extfile "$CONFIG_FILE"

# Create CA bundle (copy of the certificate for self-signed)
print_info "Creating CA bundle..."
cp "$CERTIFICATE" "$CA_BUNDLE"

# Set proper permissions
chmod 600 "$PRIVATE_KEY"
chmod 644 "$CERTIFICATE"
chmod 644 "$CA_BUNDLE"

# Clean up temporary files
rm -f "$CSR_FILE" "$CONFIG_FILE"

print_success "Self-signed certificate generated successfully!"
echo ""
print_info "Files created:"
echo "  Private key:  $PRIVATE_KEY"
echo "  Certificate:  $CERTIFICATE"
echo "  CA Bundle:    $CA_BUNDLE"
echo ""

# Show certificate details
print_info "Certificate details:"
echo "----------------------------------------"
openssl x509 -in "$CERTIFICATE" -text -noout | grep -A 2 "Subject:"
openssl x509 -in "$CERTIFICATE" -text -noout | grep -A 5 "Subject Alternative Name"
echo "----------------------------------------"
echo ""

# Show certificate validity
print_info "Certificate validity:"
openssl x509 -in "$CERTIFICATE" -noout -dates
echo ""

# Show certificate fingerprint
print_info "Certificate fingerprint (SHA256):"
openssl x509 -in "$CERTIFICATE" -noout -fingerprint -sha256
echo ""

# Usage instructions
print_info "Usage instructions:"
echo ""
echo "1. For Terraform Azure Key Vault, the files are already in the correct location"
echo ""
echo "2. For web servers (nginx, apache), use:"
echo "   SSL Certificate: $CERTIFICATE"
echo "   SSL Private Key: $PRIVATE_KEY"
echo ""
echo "3. For Docker containers, mount the certs directory:"
echo "   docker run -v \$(pwd)/certs:/etc/ssl/certs ..."
echo ""
echo "4. To verify the certificate:"
echo "   openssl x509 -in $CERTIFICATE -text -noout"
echo ""
echo "5. To test with curl:"
echo "   curl -k https://$DOMAIN"
echo ""

print_warning "IMPORTANT: This is a self-signed certificate!"
print_warning "- Browsers will show security warnings"
print_warning "- Use only for development/testing"
print_warning "- For production, get a certificate from a trusted CA"

print_success "Certificate generation completed!"


