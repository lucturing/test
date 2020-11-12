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
class CxAttachment < ApplicationRecord
  belongs_to :cx_email
  belongs_to :admin

  def signed_url
    SecureFiles::CxUploader.get_url_for(file_name)
  end

  def tempfile_path
    temp_path = "#{Rails.root}/tmp/#{file_name}"
    remote_obj = SecureFiles::CxUploader.get_object_for(file_name)
    if remote_obj
      remote_obj.get(response_target: temp_path)
      temp_path
    else
      nil
    end
  end

  def tempfile
    @tempfile ||= File.new(tempfile_path)
  end

  def file_contents
    @file_contents ||= File.read(tempfile_path)
  end

  def content_type
    ext = file_name.split('.').last
    if ext == 'csv'
      'text/csv'
    elsif ext.in?(%w[png jpg jpeg gif bmp])
      "image/#{ext}"
    elsif ext == 'pdf'
      'application/pdf'
    elsif ext == '.doc'
      'application/msword'
    elsif ext == '.docx'
      'application/fnd.openxmlformats-officedocument.wordprocessingml.document'
    elsif ext == 'xls'
      'application/vnd.ms-excel'
    elsif ext == 'xlsx'
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
    else
      'text/plain'
    end
  end
end
