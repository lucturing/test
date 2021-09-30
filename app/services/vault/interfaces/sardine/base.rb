module Vault
  module Interfaces
    module Sardine
      class Base
        attr_reader :client

        def initialize(client:)
          @client = client
        end

        def in_milliseconds(timestamp)
          formattable =
            if timestamp.is_a? DateTime
              timestamp
            else
              timestamp.to_datetime
            end

          formattable.strftime('%Q').to_i
        end
      end
    end
  end
end
