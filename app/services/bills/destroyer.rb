module Bills
  class Destroyer
    attr_reader :bill, :user

    def initialize(bill:, user:)
      @bill = bill
      @user = user
    end

    def process
      bill.cancel_upcoming_payments(user: user)
      bill.update(deleted_at: Time.now.utc, deleter: user)
    end
  end
end
