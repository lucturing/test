module Tiers
  module Disablers
    class DirectDeposit
      attr_reader :obj, :opts

      def initialize(obj:, opts: {})
        @obj = obj
      end

      def process
        return true # disable for now
        return unless obj.is_a?(Account)

        Tiers::Enablers::DirectDeposit::FEATURES.map do |feature|
          obj.bank_features.find_by(name: feature).disable!
        end
      end
    end
  end
end
