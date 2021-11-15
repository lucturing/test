module Vault
  module Interfaces
    module Box
      class Base
        attr_reader :client

        def initialize(client: nil)
          @client = client || Adapters::Box.adapter
        end
      end
    end
  end
end
