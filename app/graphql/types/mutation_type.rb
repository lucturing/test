class Types::MutationType < Types::BaseObject
  field :check_pending_invitation, mutation: Mutations::CheckPendingInvitation
  field :claim_invitation, mutation: Mutations::ClaimInvitation
  field :create_invitation, mutation: Mutations::CreateInvitation
  field :create_pin, mutation: Mutations::CreatePin
  field :create_user, mutation: Mutations::CreateUser
  field :edit_user, mutation: Mutations::EditUser
  field :edit_password, mutation: Mutations::EditPassword
  field :login, mutation: Mutations::Login
  field :reset_password, mutation: Mutations::ResetPassword
  field :send_invitation_code, mutation: Mutations::SendInvitationCode
  field :send_password_reset, mutation: Mutations::SendPasswordReset
  field :submit_account_application, mutation: Mutations::SubmitAccountApplication
end