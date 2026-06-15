import os
import glob

def replace_in_file(filepath):
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()

    new_content = content.replace('ريال', 'جنيه').replace('ر.س', 'ج.س')

    if new_content != content:
        with open(filepath, 'w', encoding='utf-8') as f:
            f.write(new_content)
        print(f"Updated: {filepath}")

if __name__ == '__main__':
    for path in glob.glob('lib/**/*.dart', recursive=True):
        replace_in_file(path)
