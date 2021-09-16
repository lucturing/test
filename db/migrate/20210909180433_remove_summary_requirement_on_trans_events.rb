class RemoveSummaryRequirementOnTransEvents < ActiveRecord::Migration[6.1]
  def change
    change_column :tran_events, :summary, :string, null: true
  end
end
