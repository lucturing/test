module Reports
  module Handlers
    class FeeRow
      include MathHelper
      include ApplicationHelper
      attr_reader :ia, :generation_date

      def initialize(ia:, generation_date:)
        @ia = ia
        @generation_date = generation_date
      end

      def to_h
        row_data
      end

      def row_data
        {
          'ID' => ia.id,
          'From ID' => ia.from&.id,
          'From Mask' => ia.from&.mask,
          'To ID' => ia.to&.id,
          'To Mask' => ia.to&.mask,
          'Amount' => cents_to_dollars_string(ia.amount_in_cents),
          'Code' => ia.code,
          'Source Type' => ia.source_type,
          'Processed At' => ia.processing_completed_at&.to_date
        }
      end
    end
  end
end
