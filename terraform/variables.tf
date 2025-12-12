variable "public_key_material" {
  description = "The public SSH key to be used for all regions"
  type        = string
  default     = "ssh-rsa AAAAB3NzaC1yc2EAAAADAQABAAABAQC7G7Kh34bN6bjc4UhagAFfgcIU8DgXn1d7KEM5ikTKgkx1T/qB55sp6jGcSHtxbqm4I6Wu4TSDjul9jkxe4t6ThjZEBPeeqNoeSEzqaVhRXxM8cDyX9F+f+UtxPB/KNCTYy03rpLV6dsFqwdxrFPtZsWfokcQSqGlMhkz76iHwo26CtnK+EhKktot6JxudfmdQMEmoxur7RZQHcUBGcrLPiY15u2ZL1Qneil6S8yTWYgkOi9OLt8keX7Vg7w8fxqVY/s/vcqVJuZzRW6cTo88Ekp5brWVpmtKdztlr+zdJ65jEfV06Q6jZHGKjwfcU0AcZmFbBsc0EUs/r9wkfjPG9 testppkkey"
}

variable "domain_name" {
  description = "The domain name for the certificate lookups"
  type        = string
  default     = "app.awsimmortal.xyz"
}