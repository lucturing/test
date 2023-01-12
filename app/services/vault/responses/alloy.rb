module Vault
  module Responses
    class Alloy < Vault::Responses::Generic
      def alloy_success?
        status == 201
      end
    end
  end
end
