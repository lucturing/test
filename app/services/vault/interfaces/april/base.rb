module Vault
  module Interfaces
    module April
      class Base
        attr_reader :client

        def initialize(client: nil)
          @client = client || Adapters::AprilApi.adapter
        end
      end
    end
  end
end
