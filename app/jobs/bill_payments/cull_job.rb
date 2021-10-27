module BillPayments
  class CullJob < ActiveJob::Base
    queue_as :low

    def perform
      BillPayment.cull_extended_unpaid
    end
  end
end
