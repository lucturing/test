class AddAccountIdToTraces < ActiveRecord::Migration[7.0]
  def change
    add_reference :traces, :account, index: true
  end
end
