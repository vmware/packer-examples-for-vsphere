# Lints the Terraform modules with the bundled Terraform ruleset. The modules only use the vSphere and
# HCP providers, so the cloud provider rulesets in the Super-Linter default are not needed.

config {
  call_module_type = "none"
}

plugin "terraform" {
  enabled = true
  preset  = "recommended"
}
