# Rewritten from /usr/share/hq/openbao.hcl on each boot.
api_addr     = "https://bao.internal.@DOMAIN@"
cluster_addr = "http://127.0.0.1:8201"

listener "tcp" {
  address                            = "127.0.0.1:8200"
  tls_disable                        = true
  x_forwarded_for_authorized_addrs   = "127.0.0.1"
  x_forwarded_for_reject_not_present = false
}

storage "raft" {
  path    = "/var/lib/openbao"
  node_id = "hq"
}

seal "static" {
  current_key_id = "1"
  current_key    = "file:///run/credentials/openbao.service/unseal_key"
}

audit "file" "journal" {
  options {
    file_path = "stdout"
  }
}
