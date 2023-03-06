class CreateSmartBillsUserFeature < ActiveRecord::Migration[6.1]
  def change
    UserFeature.create(
      name: 'smart_bills',
      description: 'Allows a user to create new smart bills'
    )
  end
end
