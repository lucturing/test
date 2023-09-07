class CreatePromptTemplateVersions < ActiveRecord::Migration[7.0]
  def change
    create_table :prompt_template_versions do |t|
      t.text :prompt
      t.string :description

      t.timestamps
    end
  end
end
