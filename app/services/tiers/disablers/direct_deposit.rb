module Tiers
  module Disablers
    class DirectDeposit
      attr_reader :obj, :opts

      def initialize(obj:, opts: {})
        @obj = obj
        @opts = OpenStruct.new(opts)
      end

      def process
        return unless obj.is_a?(Account)

        obj.bank_features.find_by(name: Bank::MRDC_FEATURE).disable!
        obj.bank_features.find_by(name: Bank::WIRES_FEATURE).disable!
      end
    end
  end
end
