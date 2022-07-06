class BackfillBillSchedules < ActiveRecord::Migration[6.1]
  def change
    Bill.active.find_each do |bill|
      bill.update!(cached_schedule: bill.schedule)
    end
  end
end
