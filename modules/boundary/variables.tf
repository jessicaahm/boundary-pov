variable "boundary_admin" {
  type        = string
  description = "Friendly name prefix for resource naming"
}

variable "boundary_pwd" {
  type        = string
  sensitive   = true
  description = "Friendly name prefix for resource naming"
}