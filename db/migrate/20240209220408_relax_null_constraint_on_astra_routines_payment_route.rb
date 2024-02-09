class RelaxNullConstraintOnAstraRoutinesPaymentRoute < ActiveRecord::Migration[7.0]
  def change
    change_column_null :astra_routines, :payment_route, true
    change_column_null :astra_routines, :blocked, true
    change_column_null :astra_routines, :debit_fee_percent, true
  end
end
