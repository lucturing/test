module Bills
  class Destroyer
    attr_reader :bill, :user

    def initialize(bill:, user:)
      @bill = bill
      @user = user
    end

    def process(destroy_external_account: true)
      bill.update(deleted_at: Time.now.utc, deleter: user)
      bill.cancel_upcoming_payments(user: user)
      if bill.source_type == 'ExternalAccount' && destroy_external_account
        ExternalAccounts::Destroyer.new(
          external_account: bill.source,
          user: user
        ).process
      end
      bill
    end
  end
end
