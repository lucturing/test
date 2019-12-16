class Types::MutationType < Types::BaseObject
  field :edit_password, mutation: Mutations::EditPassword
  field :login, mutation: Mutations::Login
end