# frozen_string_literal: true

class Types::QueryType < Types::BaseObject
  field :check_email_status, resolver: Resolvers::CheckEmailStatus
  field :ping, resolver: Resolvers::Ping
end