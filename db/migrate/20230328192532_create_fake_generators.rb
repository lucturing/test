class CreateFakeGenerators < ActiveRecord::Migration[6.1]
  def change
    create_table :fake_generators do |t|
      t.string :job_type
      t.jsonb :job_data
      t.jsonb :result_data
      t.datetime :processed_at

      t.timestamps
    end
  end
end
