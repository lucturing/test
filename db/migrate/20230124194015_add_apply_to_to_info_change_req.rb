class AddApplyToToInfoChangeReq < ActiveRecord::Migration[6.1]
  def change
    add_column :info_change_requests,
               :apply_to,
               :text,
               array: true,
               null: false,
               default: []
  end
end
