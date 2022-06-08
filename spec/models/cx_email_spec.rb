# == Schema Information
#
# Table name: cx_emails
#
#  id              :bigint           not null, primary key
#  archived_at     :datetime
#  content         :text             not null
#  context         :string           not null
#  delivered_at    :datetime
#  direction       :string           not null
#  from            :string           not null
#  reply_token     :string
#  sender_type     :string
#  status_code     :integer
#  subject         :string           not null
#  to              :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#  archived_by_id  :integer
#  conversation_id :integer
#  root_email_id   :integer
#  sender_id       :integer
#
# Indexes
#
#  index_cx_emails_on_archived_at                (archived_at)
#  index_cx_emails_on_conversation_id            (conversation_id)
#  index_cx_emails_on_from                       (from)
#  index_cx_emails_on_root_email_id              (root_email_id)
#  index_cx_emails_on_sender_type_and_sender_id  (sender_type,sender_id)
#
require 'rails_helper'

RSpec.describe CxEmail, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
