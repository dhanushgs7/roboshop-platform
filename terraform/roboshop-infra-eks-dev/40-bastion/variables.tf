variable "project" {
    default = "roboshop"
}

variable "environment" {
    default = "dev"
}

variable "bastion_instance_type" {
    default = "t3.micro"
}

variable "bastion_ami" {
    default = "ami-0c101f26f147fa7fd" # AL2023 in us-east-1 - update to your preferred AMI
}
