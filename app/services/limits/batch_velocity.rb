module Limits
  class BatchVelocity
    class BatchVelocityError < StandardError
    end

    attr_reader :batch, :account, :limit_type

    def initialize(batch:, account:, limit_type:)
      @batch = batch
      @account = account
      @limit_type = limit_type
    end

    def get_velocity
      if respond_to?("get_velocity_#{limit_type}")
        send("get_velocity_#{limit_type}")
      else
        raise BatchVelocityError.new(
                "undefined velocity finder for #{limit_type}"
              )
      end
    end

    def xfers
      Transfer
        .where(
          account: account,
          batch: batch,
          limit_type: limit_type,
          bypass_ach_limit: false
        )
        .not_canceled
        .not_errored
    end

    def get_velocity_ach_debit
      xfers.sum(:amount_in_cents)
    end

    def get_velocity_ach_credit
      xfers.sum(:amount_in_cents)
    end

    def get_velocity_wire
      xfers.sum(:amount_in_cents)
    end
  end
end
