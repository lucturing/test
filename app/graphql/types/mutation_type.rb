class Types::MutationType < Types::BaseObject
  field :create_pin, mutation: Mutations::CreatePin
  field :create_user, mutation: Mutations::CreateUser
  field :edit_password, mutation: Mutations::EditPassword
  field :login, mutation: Mutations::Login
  field :submit_account_application, mutation: Mutations::SubmitAccountApplication
end