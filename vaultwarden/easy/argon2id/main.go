// Command argon2id prints an Argon2id hash, in PHC format with Bitwarden's
// default parameters, of the line on stdin.
package main

import (
	"bufio"
	"crypto/rand"
	"encoding/base64"
	"fmt"
	"os"
	"strings"

	"golang.org/x/crypto/argon2"
)

func main() {
	line, _ := bufio.NewReader(os.Stdin).ReadString('\n')
	pw := strings.TrimSuffix(line, "\n")
	if pw == "" {
		fmt.Fprintln(os.Stderr, "argon2id: no password on stdin")
		os.Exit(1)
	}
	salt := make([]byte, 16)
	rand.Read(salt)
	key := argon2.IDKey([]byte(pw), salt, 3, 65540, 4, 32)
	b64 := base64.RawStdEncoding.EncodeToString
	fmt.Printf("$argon2id$v=%d$m=65540,t=3,p=4$%s$%s\n", argon2.Version, b64(salt), b64(key))
}
