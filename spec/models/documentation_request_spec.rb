# == Schema Information
#
# Table name: documentation_requests
#
#  id                  :bigint           not null, primary key
#  completed_at        :datetime
#  docs_uploaded_at    :datetime
#  file_request_link   :string
#  internal_note       :string
#  reminder_sent_at    :datetime
#  requested_documents :text             default([]), is an Array
#  sent_at             :datetime
#  source_type         :string
#  created_at          :datetime         not null
#  updated_at          :datetime         not null
#  companion_id        :integer
#  folder_id           :string
#  source_id           :bigint
#  user_id             :bigint           not null
#
# Indexes
#
#  index_documentation_requests_on_companion_id               (companion_id)
#  index_documentation_requests_on_source_type_and_source_id  (source_type,source_id) UNIQUE
#  index_documentation_requests_on_user_id                    (user_id)
#
require 'rails_helper'

RSpec.describe DocumentationRequest, type: :model do
  describe '#rendered_docs' do
    pending
  end
  describe '#can_send_reminder?' do
    pending
  end
  describe '#docs_uploaded?' do
    pending
  end
  describe '#no_longer_required?' do
    pending
  end
end
