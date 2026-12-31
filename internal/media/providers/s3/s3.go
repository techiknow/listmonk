package s3

import (
	"errors"
	"io"
	"time"

	"github.com/knadh/listmonk/internal/media"
)

var errS3Disabled = errors.New("S3 external egress is disabled")

// Opt represents AWS S3 specific params.
type Opt struct {
	URL        string        `koanf:"url"`
	PublicURL  string        `koanf:"public_url"`
	AccessKey  string        `koanf:"aws_access_key_id"`
	SecretKey  string        `koanf:"aws_secret_access_key"`
	Region     string        `koanf:"aws_default_region"`
	Bucket     string        `koanf:"bucket"`
	BucketPath string        `koanf:"bucket_path"`
	BucketType string        `koanf:"bucket_type"`
	Expiry     time.Duration `koanf:"expiry"`
	RootURL    string        `koanf:"root_url"`
}

// Client implements `media.Store` for S3 provider (disabled).
type Client struct{}

// NewS3Store is disabled to prevent outbound S3 egress.
func NewS3Store(opt Opt) (media.Store, error) {
	return nil, errS3Disabled
}

func (c *Client) Put(name string, cType string, file io.ReadSeeker) (string, error) {
	return "", errS3Disabled
}

func (c *Client) GetURL(name string) string {
	return ""
}

func (c *Client) GetBlob(uurl string) ([]byte, error) {
	return nil, errS3Disabled
}

func (c *Client) Delete(name string) error {
	return errS3Disabled
}
