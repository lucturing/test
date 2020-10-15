# == Schema Information
#
# Table name: cx_attachments
#
#  id          :bigint           not null, primary key
#  file_name   :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#  admin_id    :integer          not null
#  cx_email_id :integer          not null
#
# Indexes
#
#  index_cx_attachments_on_admin_id     (admin_id)
#  index_cx_attachments_on_cx_email_id  (cx_email_id)
#
require 'rails_helper'

RSpec.describe CxAttachment, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
