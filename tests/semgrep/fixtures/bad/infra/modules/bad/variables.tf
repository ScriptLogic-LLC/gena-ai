# gena-ai-sensitive-var-for-tokens — secret-looking name, string, NOT sensitive. MUST flag.
variable "api_token" {
  type = string
}

# Same, with attributes in a different order (type after description). MUST flag.
variable "private_key" {
  description = "bad"
  type        = string
}
