class ChangeMrConvoSource < ActiveRecord::Migration[7.0]
  def change
    Conversation.where(source_type: 'DocumentationRequest').map do |convo|
      dr = convo.source
      person_app = dr.source
      convo.update(source: person_app)
    end
  end
end
