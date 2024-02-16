module Vault
  module Interfaces
    module Astra
      class Base
        attr_reader :client

        def initialize(client: nil)
          @client = client || Adapters::AstraApi.adapter
        end
      end
    end
  end
end
