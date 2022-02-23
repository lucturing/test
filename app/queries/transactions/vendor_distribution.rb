module Transactions
  class VendorDistribution
    RECORD_LIMIT = 100

    def distribution
      distribution = {}

      tx.map do |transaction|
        n = transaction.name.downcase.strip
        distribution[n] = 1 unless distribution.has_key?(n)
        distribution[n] += 1
      end
      distribution = distribution.sort_by { |name, amt| -amt }

      distribution[0...RECORD_LIMIT].to_h
    end

    private

    def tx
      @transactions =
        ::Tran
          .where.not(external_trace_id: nil)
          .where(vendor_matcher_id: nil, transfer_id: nil)
    end
  end
end
