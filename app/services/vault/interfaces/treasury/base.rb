module Vault
  module Interfaces
    module Treasury
      class Base
        attr_reader :client

        def initialize(client:)
          @client = client
        end
      end
    end
  end
end
