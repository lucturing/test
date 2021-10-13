class DropRiskAssessments < ActiveRecord::Migration[6.1]
  def change
    drop_table :risk_assessments, if_exists: true
  end
end
