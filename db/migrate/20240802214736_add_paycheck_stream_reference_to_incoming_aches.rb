class AddPaycheckStreamReferenceToIncomingAches < ActiveRecord::Migration[7.0]
  def change
    add_reference :incoming_ach_data, :paycheck_stream, null: true
  end
end
