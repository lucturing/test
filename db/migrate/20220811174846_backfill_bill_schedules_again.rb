class BackfillBillSchedulesAgain < ActiveRecord::Migration[6.1]
  def change
    Bill.active.find_each do |bill|
      next unless bill.valid?
      
      bill.update!(cached_schedule: bill.historical_and_upcoming_schedule)
    end
  end
end
