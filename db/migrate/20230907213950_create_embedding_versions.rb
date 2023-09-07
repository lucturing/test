class CreateEmbeddingVersions < ActiveRecord::Migration[7.0]
  def change
    create_table :embedding_versions do |t|
      t.string :description
      t.timestamps
    end
  end
end
