# == Schema Information
#
# Table name: documentation_requests
#
#  id                  :bigint           not null, primary key
#  completed_at        :datetime
#  file_request_link   :string
#  internal_note       :string
#  reminder_sent_at    :datetime
#  requested_documents :text             default([]), is an Array
#  sent_at             :datetime
#  source_type         :string
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  folder_id           :string
#  source_id           :bigint
#  user_id             :bigint           not null
#
# Indexes
#
#  index_documentation_requests_on_source_type_and_source_id  (source_type,source_id) UNIQUE
#  index_documentation_requests_on_user_id                    (user_id)
#
require 'redcarpet'

class DocumentationRequest < ApplicationRecord
  belongs_to :user
  belongs_to :source, polymorphic: true, optional: true

  def rendered_docs
    Redcarpet::Markdown
      .new(Redcarpet::Render::HTML, hard_wrap: true)
      .render(requested_documents.join(''))
  end
end
