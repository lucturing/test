class Types::MutationType < Types::BaseObject
  field :create_user, mutation: Mutations::CreateUser
  field :edit_password, mutation: Mutations::EditPassword
  field :login, mutation: Mutations::Login
end