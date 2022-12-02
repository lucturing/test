module Vault
  module Interfaces
    module Alloy
      class Base
        attr_reader :client

        def initialize(client: nil)
          @client = client || Adapters::AlloyApi.adapter
        end
      end
    end
  end
end
