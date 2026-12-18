variable "location" {
  type        = string
  description = "Région Azure autorisée par l'abonnement"
  default     = "swedencentral"
}
variable "project" {
  type    = string
  default = "tasksdevops"
}
variable "vm_size" {
  type    = string
  default = "Standard_B2ls_v2"
}
variable "admin_username" {
  type    = string
  default = "azureuser"
}
variable "ssh_public_key_path" {
  type    = string
  default = "~/.ssh/azure_rsa.pub"
}
variable "my_ip_cidr" {
  type        = string
  description = "Votre IP publique en CIDR, ex: 41.226.10.20/32"
}
