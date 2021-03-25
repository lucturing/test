class CreateSurveyResponses < ActiveRecord::Migration[6.0]
  def change
    create_table :survey_responses do |t|
      t.references :user, index: true
      t.boolean :dismissed, default: false
      t.string :survey_version, null: false
      t.jsonb :results

      t.timestamps null: false
    end
  end
end
