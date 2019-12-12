# frozen_string_literal: true

class Types::QueryType < Types::BaseObject
  field :ping, resolver: Resolvers::Ping
end