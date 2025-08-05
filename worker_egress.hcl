disable_mlock = true

listener "tcp" {
  address = "0.0.0.0:9202"
  purpose = "proxy"
}

worker {
  initial_upstreams = ["20.115.208.0:9202"] 
  auth_storage_path = "/home/ubuntu/boundary/worker2"
  tags {
    type = ["worker2", "downstream"]
  }
}
