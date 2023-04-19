require 'rails_helper'

RSpec.describe Kyc::ManualReview::FileRequestGenerator do
  let(:doc_req) { create :documentation_request }

  subject { described_class.new(doc_req) }

  describe '#process' do
    let(:template_id) { 123 }
    let(:manual_review_folder_id) { 456 }
    let(:user_folder_id) { 789 }
    let(:folder_resp) { build :box_api_response, body: { id: user_folder_id } }
    let(:file_req_resp) do
      build :box_api_response, body: { url: 'request_url' }
    end

    before do
      stub_const("#{described_class.name}::TEMPLATE_REQUEST_ID", template_id)
      stub_const(
        "#{described_class.name}::PARENT_FOLDER_ID",
        manual_review_folder_id
      )

      allow_any_instance_of(Vault::Adapters::Box).to receive(:post).and_return(
        folder_resp,
        file_req_resp
      )
    end

    context 'api failure for folder creation' do
      let(:folder_resp) { build :box_api_response, status: 400, body: '' }

      it 'creates an error log' do
        expect { subject.process }.to(change { ErrorLog.count }.by(1))
      end
    end

    context 'api failure for file request creation' do
      let(:file_req_resp) { build :box_api_response, status: 400, body: '' }

      it 'creates an error log' do
        expect { subject.process }.to(change { ErrorLog.count }.by(1))
      end
    end

    it 'creates a new folder, named correctly under the correct parent' do
      expect_any_instance_of(Vault::Adapters::Box).to receive(:post)
        .with(
          resource: '/2.0/folders',
          data: {
            name:
              "#{doc_req.user.name} - #{Time.current.in_time_zone('EST').strftime('%Y %b %-d %H:%M %Z')}",
            parent: {
              id: manual_review_folder_id
            }
          }
        )
        .and_return(folder_resp)
      subject.process
    end

    context 'user name contains invalid characters' do
      before { doc_req.user.pfm_user.update(last_name: 'B/C \\im smart') }
      it 'creates a new folder, named correctly under the correct parent' do
        expect_any_instance_of(Vault::Adapters::Box).to receive(:post)
          .with(
            resource: '/2.0/folders',
            data: {
              name:
                "#{doc_req.user.first_name} B C im smart - #{Time.current.in_time_zone('EST').strftime('%Y %b %-d %H:%M %Z')}",
              parent: {
                id: manual_review_folder_id
              }
            }
          )
          .and_return(folder_resp)
        subject.process
      end
    end

    it 'creates a new file request based off an existing one' do
      expect_any_instance_of(Vault::Adapters::Box).to receive(:post)
        .with(
          resource: "/2.0/file_requests/#{template_id}/copy",
          data: {
            folder: {
              id: user_folder_id,
              type: 'folder'
            }
          }
        )
        .and_return(file_req_resp)

      subject.process
    end

    it 'stores file request information on the doc request' do
      expect { subject.process }.to change {
        doc_req.slice(:file_request_link, :folder_id)
      }.to(
        {
          'file_request_link' =>
            "#{described_class::FILE_REQUEST_HOST}/request_url",
          'folder_id' => user_folder_id.to_s
        }
      )
    end
  end
end
