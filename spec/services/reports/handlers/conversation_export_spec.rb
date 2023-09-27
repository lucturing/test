require 'rails_helper'

RSpec.describe Reports::Handlers::ConversationExport do
  let!(:conversation) { create :conversation, :with_cx }
  let!(:asset_comment) do
    create(
      :comment,
      conversation: conversation,
      creator: user1,
      asset: create(:asset, creator: user1),
      format: 'image'
    )
  end
  let(:admin) { conversation.assigned_admin }
  let(:user1) { conversation.users.first }
  let(:user2) { conversation.users.last }
  let!(:report) do
    create(
      :report,
      name: described_class::REPORT_NAME,
      requester: admin,
      params: {
        conversationId: conversation.id
      }
    )
  end

  subject { described_class.new(report: report) }

  describe '#csv' do
    it 'exports the right info from a conversation' do
      expect(subject.csv.to_s).to eq <<~CSV
        Participant,Timestamp,Message
        #{user1.name},#{conversation.comments.first.created_at},#{conversation.comments.first.body}
        #{admin.name} (CX),#{conversation.comments.second.created_at},#{conversation.comments.second.body}
        #{user2.name},#{conversation.comments.third.created_at},#{conversation.comments.third.body}
        #{admin.name} (CX),#{conversation.comments.fourth.created_at},#{conversation.comments.fourth.body}
        #{user1.name},#{conversation.comments.fifth.created_at},#{user1.name} uploaded an image.
      CSV
    end
  end

  describe '#process' do
    let(:temp_file) { subject.send(:temp_file) }
    let(:processor) do
      instance_double('SecureFiles::AdminReportUploader', process: nil)
    end

    before do
      allow(SecureFiles::AdminReportUploader).to receive(:new)
        .with(file: temp_file, report: report)
        .and_return(processor)
    end

    it 'uploads the report to S3' do
      expect(SecureFiles::AdminReportUploader).to receive(:new)
        .with(file: temp_file, report: report)
        .and_return(processor)
      subject.process
    end

    it 'sets the processed_at timestamp on the report' do
      allow(processor).to receive(:process) {
        report.update!(output_url: 'real_url')
      }
      expect { subject.process }.to change { report.reload.processed_at }
    end

    it 'instruments an error if S3 upload is unsuccessful' do
      expect(Raven).to receive(:capture_message).with(
        'Report could not finish processing',
        { id: report.id }
      )
      expect { subject.process }.to_not change { report.reload.processed_at }
    end
  end
end
