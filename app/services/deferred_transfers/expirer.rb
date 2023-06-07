module DeferredTransfers
  class Expirer
    attr_reader :deferred_transfer

    alias obj deferred_transfer

    def initialize(deferred_transfer:)
      @deferred_transfer = deferred_transfer
    end

    def process
      if obj.processed_at || obj.expired_at || obj.status != 'pending'
        return false
      end
      obj.update(expired_at: Time.current, status: 'expired')
    end
  end
end
