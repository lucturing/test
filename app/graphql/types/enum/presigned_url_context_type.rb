module Types
  module Enum
    class PresignedUrlContextType < Base
      graphql_name 'PresignedUrlContextType'
      description 'Contexts for presigned upload urls'

      value 'user'
      value 'check'
    end
  end
end
