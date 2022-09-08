module Bills
  class ConvertBillReserve
    attr_reader :bill, :errors
    delegate :bill_reserve, to: :bill, allow_nil: true

    def initialize(bill:)
      @bill = bill
      @errors = []
    end

    def process(count: 0)
      RedisMutex.with_lock("#{self.class.name}.process.#{bill.id}") do
        if bill.reload.smart_reserve?
          disable_bill_reserve_subaccount
        elsif bill.manual_reserve?
          enable_bill_reserve_subaccount
        end

        bill
          .account
          .users
          .each do |user|
            Notifications::Event.instrument(
              Notifications::Event::GENERAL_BILL_UPDATE,
              id: bill.id,
              account_id: bill.account.id,
              user_id: user.id
            )
          end
      end
    rescue RedisMutex::LockError => err
      # Try up to 3 times; if this fails something is causing serious race conditions
      raise err if count >= 3

      process(count: count + 1)
    end

    private

    def enable_bill_reserve_subaccount
      if bill_reserve.blank?
        bill.create_bill_reserve(
          creator: bill.creator,
          account: bill.account,
          purpose: BillReserve::PURPOSE,
          nickname: bill.name
        )
      elsif bill_reserve.archived?
        bill_reserve.update(
          archiver: nil,
          archived_at: nil,
          soft_archived_at: nil
        )
      else
        return true
      end
    end

    def disable_bill_reserve_subaccount
      if bill_reserve.blank? || bill_reserve.archived?
        return true
      else
        Subaccounts::Archiver.new(
          subaccount: bill_reserve,
          archiver: bill.creator
        ).process
      end
    end
  end
end
