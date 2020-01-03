# frozen_string_literal: true

class Types::QueryType < Types::BaseObject
  field :check_email_status, resolver: Resolvers::CheckEmailStatus
  field :current_user, Types::UserType, null: true
  field :ping, resolver: Resolvers::Ping
end