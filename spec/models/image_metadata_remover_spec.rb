require 'rails_helper'

RSpec.describe ImageMetadataRemover do
  describe '#call' do
    it 'Active Storageに添付できるハッシュを返すこと' do
      uploaded_image = fixture_file_upload(
        Rails.root.join('spec/fixtures/files/test_metadata.jpg'),
        'image/jpeg'
      )

      image_attributes = described_class.new(uploaded_image, content_type: 'image/jpeg').call

      expect(image_attributes).to include(:io, :filename, :content_type)
      expect(image_attributes[:filename]).to eq('test_metadata.jpg')
      expect(image_attributes[:content_type]).to eq('image/jpeg')
    end

    it 'ExifとGPS情報が削除され、ICCプロファイルが保持されていること' do
      uploaded_image = fixture_file_upload(
        Rails.root.join('spec/fixtures/files/test_metadata.jpg'),
        'image/jpeg'
      )

      original_image = Vips::Image.new_from_file(uploaded_image.tempfile.path)
      image_attributes = described_class.new(uploaded_image, content_type: 'image/jpeg').call
      image = Vips::Image.new_from_buffer(image_attributes[:io].read, '')

      expect(image.get_fields.grep(/gps/i)).to be_empty
      expect(image.get_fields.grep(/exif/i)).to be_empty
      expect(image.get_fields).to include('icc-profile-data')
      expect(image.get('icc-profile-data')).to eq(original_image.get('icc-profile-data'))
    end

    it 'Orientationに従って画素の向きが補正されること' do
      uploaded_image = fixture_file_upload(
        Rails.root.join('spec/fixtures/files/orientation-6.jpg'),
        'image/jpeg'
      )

      image_attributes = described_class.new(uploaded_image, content_type: 'image/jpeg').call
      image = Vips::Image.new_from_buffer(image_attributes[:io].read, '')

      expect(image.width).to eq(800)
      expect(image.height).to eq(600)
      expect(image.get_fields.grep(/orientation/i)).to be_empty
    end

    it '透過PNGの透過情報が保持されること' do
      uploaded_image = fixture_file_upload(
        Rails.root.join('spec/fixtures/files/transparent.png'),
        'image/png'
      )

      image_attributes = described_class.new(uploaded_image, content_type: 'image/png').call
      image = Vips::Image.new_from_buffer(image_attributes[:io].read, '')

      expect(image.bands).to eq(4)
    end

    it 'JPEG名の透過PNGをPNGとして出力し、透過情報を保持すること' do
      uploaded_image = Rack::Test::UploadedFile.new(
        Rails.root.join('spec/fixtures/files/transparent.png'),
        'image/jpeg',
        original_filename: 'transparent.jpg'
      )

      image_attributes = described_class.new(uploaded_image, content_type: 'image/png').call
      image = Vips::Image.new_from_buffer(image_attributes[:io].read, '')

      expect(image_attributes[:filename]).to eq('transparent.png')
      expect(image_attributes[:content_type]).to eq('image/png')
      expect(image.bands).to eq(4)
    end
  end
end
