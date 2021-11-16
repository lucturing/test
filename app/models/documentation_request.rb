# == Schema Information
#
# Table name: documentation_requests
#
#  id                  :bigint           not null, primary key
#  completed_at        :datetime
#  file_request_link   :string
#  internal_note       :string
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
class DocumentationRequest < ApplicationRecord
  belongs_to :user
  belongs_to :source, polymorphic: true, optional: true
end
