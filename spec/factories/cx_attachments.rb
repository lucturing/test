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
FactoryBot.define do
  factory :cx_attachment do
    cx_email_id { 1 }
    admin_id { 1 }
    file_name { "MyString" }
  end
end
