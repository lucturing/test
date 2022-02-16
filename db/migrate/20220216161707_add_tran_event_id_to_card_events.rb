class AddTranEventIdToCardEvents < ActiveRecord::Migration[6.1]
  def change
    add_reference :card_events, :tran_event
    add_reference :card_events, :tran
  end
end
