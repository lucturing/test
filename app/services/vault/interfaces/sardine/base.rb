module Vault
  module Interfaces
    module Sardine
      class Base
        attr_reader :client

        def initialize(client:)
          @client = client
        end
      end
    end
  end
end
