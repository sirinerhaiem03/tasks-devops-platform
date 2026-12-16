variable "region" {
  type    = string
  default = "eu-west-3"
}
variable "project" {
  type    = string
  default = "tasks-devops"
}
variable "instance_type" {
  type    = string
  default = "t3.medium"
}
variable "my_ip_cidr" {
  type        = string
  description = "Votre IP publique en CIDR, ex: 41.226.x.x/32"
}
variable "public_key_path" {
  type    = string
  default = "~/.ssh/id_rsa.pub"
}
