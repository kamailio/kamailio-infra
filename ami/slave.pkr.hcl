packer {
  required_plugins {
    amazon = {
      version = ">= 1.2.8"
      source  = "github.com/hashicorp/amazon"
    }
    ansible = {
      version = "~> 1"
      source  = "github.com/hashicorp/ansible"
    }
  }
}

variable "environment" {
  type    = string
  default = "dev"
}

variable "instance_amd64_type" {
  type    = string
  default = "t3.large"
}

variable "instance_arm64_type" {
  type    = string
  default = "m6g.large"
}

variable "region" {
  type    = string
  default = "eu-central-1"
}

variable "root_volume_size_gb" {
  type    = number
  default = 32
}

source "amazon-ebs" "debian_amd64" {
  ami_name      = "kamailio-infra-amd64-slave-{{timestamp}}"
  instance_type = var.instance_amd64_type
  region        = var.region
  tags          = {
    Environment = var.environment
    Architecture = "amd64"
  }
  launch_block_device_mappings {
    device_name           = "/dev/xvda"
    volume_size           = "${var.root_volume_size_gb}"
    volume_type           = "gp2"
    delete_on_termination = true
  }
  source_ami_filter {
    filters = {
      name                = "debian-13-amd64-*"
      root-device-type    = "ebs"
      virtualization-type = "hvm"
    }
    most_recent = true
    owners      = ["136693071363"] # amazon
  }
  ssh_username = "admin"
}

source "amazon-ebs" "debian_arm64" {
  ami_name      = "kamailio-infra-arm64-slave-{{timestamp}}"
  instance_type = var.instance_arm64_type
  region        = var.region
  tags          = {
    Environment = var.environment
    Architecture = "arm64"
  }
  launch_block_device_mappings {
    device_name           = "/dev/xvda"
    volume_size           = "${var.root_volume_size_gb}"
    volume_type           = "gp2"
    delete_on_termination = true
  }
  source_ami_filter {
    filters = {
      name                = "debian-13-arm64-*"
      root-device-type    = "ebs"
      virtualization-type = "hvm"
    }
    most_recent = true
    owners      = ["136693071363"] # amazon
  }
  ssh_username = "admin"
}

build {
  name    = "kamailio-debian13-ami"
  sources = ["source.amazon-ebs.debian_amd64", "source.amazon-ebs.debian_arm64"]

  provisioner "ansible" {
    user                = "admin"
    playbook_file       = "ansible/main.yml"
    galaxy_file         = "ansible/roles/requirements.yml"
    roles_path          = "ansible/roles"
    collections_path    = "ansible/collections"
    inventory_directory = "ansible/inventory_${var.environment}"
    groups              = ["jenkins_slaves"]
    ansible_env_vars    = ["ANSIBLE_CONFIG=ansible/ansible.cfg"]
    extra_arguments     = ["--extra-vars", "\"environment=${var.environment}\""]
    # debugging
    # extra_arguments     = ["-v"]
  }
}
