module Types
  module Enum
    class BankClientType < Base
      graphql_name 'BankClientType'
      description 'One of FBO or Miser'

      value 'fbo'
      value 'miser'
    end
  end
end
