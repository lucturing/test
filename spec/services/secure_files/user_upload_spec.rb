require 'rails_helper'

RSpec.describe SecureFiles::UserUpload do
  describe '.proxy_download_url' do
    let(:key) { 'dog.png' }
    let!(:env) do
      stub_const(
        'ENV',
        {
          'IMGPROXY_KEY' => 'key',
          'IMGPROXY_URL' => 'https://imgproxy.askzeta.com',
          'IMGPROXY_SALT' => 'salt',
          'S3_USER_BUCKET' => 'bucket'
        }
      )
    end
    let(:encoded_s3_url) { 'czM6Ly9idWNrZXQv/ZG9nLnBuZw' }
    let(:path) do
      "resize:fit:1000:1000/strip_metadata:true/#{encoded_s3_url}.png"
    end
    let(:signature) do
      Base64
        .urlsafe_encode64(
          OpenSSL::HMAC.digest(
            OpenSSL::Digest.new('sha256'),
            ['key'].pack('H*'),
            "#{['salt'].pack('H*')}/#{path}"
          )
        )
        .gsub('=', '')
    end
    let(:expected) { "https://imgproxy.askzeta.com/#{signature}/#{path}" }

    it 'generates the expected URL' do
      expect(described_class.proxy_download_url(file_key: key)).to eq(expected)
    end
  end
end
