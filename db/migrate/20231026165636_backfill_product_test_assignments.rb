class BackfillProductTestAssignments < ActiveRecord::Migration[7.0]
  def change
    test = ProductTest.find_by(name: 'zeta_ads_v1')
    Account.open.find_each do |account|
      test.assigner.new(test: test, participant: account).assign
    end
  end
end
