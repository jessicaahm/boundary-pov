disable_mlock = true

hcp_boundary_cluster_id = "6a8ed9f8-d825-4274-a47e-afea7a6b1b0e"

listener "tcp" {
  address = "0.0.0.0:9202"
  purpose = "proxy"
}

worker {
  public_addr = 20.115.208.0
  auth_storage_path = "/home/ubuntu/boundary/worker1"
  tags {
    type = ["worker1", "upstream"]
  }
}
