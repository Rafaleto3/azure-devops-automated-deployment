variable "subscription_id" {
  description = "Disposable Azure subscription ID"
  type        = string
}

variable "tenant_id" {
  description = "Microsoft Entra tenant ID"
  type        = string
}

variable "location" {
  description = "Azure region; confirm resource availability and pricing"
  type        = string
  default     = "eastus"
}

variable "suffix" {
  description = "Unique 4-10 lowercase letters/digits appended to globally unique names"
  type        = string
  validation {
    condition     = can(regex("^[a-z0-9]{4,10}$", var.suffix))
    error_message = "Use 4-10 lowercase letters/digits."
  }
}

variable "confirm_lab_only" {
  description = "Explicit acknowledgement that this is an isolated, disposable authorized lab"
  type        = bool
  default     = false
  validation {
    condition     = var.confirm_lab_only
    error_message = "Set confirm_lab_only=true only after verifying the subscription, tenant, budget, and authorization."
  }
}


variable "github_repository" {
  description = "Exact GitHub OIDC repository component: owner@owner-id/repo@repo-id (immutable) or owner/repo (legacy)"
  type        = string
  validation {
    condition     = can(regex("^([A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+|[A-Za-z0-9_.-]+@[0-9]+/[A-Za-z0-9_.-]+@[0-9]+)$", var.github_repository))
    error_message = "Use exact owner@owner-id/repo@repo-id (immutable) or owner/repo (legacy), never a URL or wildcard."
  }
}

variable "deploy_app" {
  description = "Set true only after the bootstrap image is built and pushed to the lab ACR"
  type        = bool
  default     = false
}

variable "initial_image_tag" {
  description = "Existing ACR demo image tag for first deployment"
  type        = string
  default     = "bootstrap"
}
