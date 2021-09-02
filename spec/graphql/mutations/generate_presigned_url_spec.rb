require 'rails_helper'

describe Mutations::GeneratePresignedUrl do
  let(:user) { create(:user) }

  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    before do
      allow(SecureFiles::UserUpload).to receive(
        :presigned_upload_url
      ) { |filename:| filename }
    end

    it 'returns a presigned URL' do
      expect(subject.resolve(extension: 'png')).to have_attributes(
        url: "#{user.id}_#{Time.current.to_i}.png",
        key: "#{user.id}_#{Time.current.to_i}.png",
        errors: []
      )
    end
  end
end
