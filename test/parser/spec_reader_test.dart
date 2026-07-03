import 'package:test/test.dart';
import 'package:florval/src/parser/spec_reader.dart';

void main() {
  group('SpecReader', () {
    final reader = SpecReader();

    test('reads petstore.yaml fixture', () {
      final spec = reader.readFile('test/fixtures/petstore.yaml');

      expect(spec.info.title, 'Petstore');
      expect(spec.info.version, '1.0.0');
      expect(spec.paths, isNotEmpty);
      expect(spec.components?.schemas, isNotEmpty);
    });

    test('parses paths correctly', () {
      final spec = reader.readFile('test/fixtures/petstore.yaml');

      expect(spec.paths.containsKey('/pets'), isTrue);
      expect(spec.paths.containsKey('/pets/{petId}'), isTrue);
      expect(spec.paths['/pets']?.get, isNotNull);
      expect(spec.paths['/pets']?.post, isNotNull);
      expect(spec.paths['/pets/{petId}']?.get, isNotNull);
      expect(spec.paths['/pets/{petId}']?.put, isNotNull);
      expect(spec.paths['/pets/{petId}']?.delete, isNotNull);
    });

    test('parses schemas correctly', () {
      final spec = reader.readFile('test/fixtures/petstore.yaml');
      final schemas = spec.components!.schemas!;

      expect(schemas.containsKey('Pet'), isTrue);
      expect(schemas.containsKey('Category'), isTrue);
      expect(schemas.containsKey('Error'), isTrue);

      final pet = schemas['Pet']!;
      expect(pet.properties, isNotNull);
      expect(pet.properties!.containsKey('id'), isTrue);
      expect(pet.properties!.containsKey('name'), isTrue);
    });

    test('parses operation responses', () {
      final spec = reader.readFile('test/fixtures/petstore.yaml');
      final listPets = spec.paths['/pets']!.get!;

      expect(listPets.operationId, 'listPets');
      expect(listPets.responses.containsKey('200'), isTrue);
      expect(listPets.responses.containsKey('400'), isTrue);
      expect(listPets.responses.containsKey('500'), isTrue);
    });

    test('throws on nonexistent file', () {
      expect(
        () => reader.readFile('nonexistent.yaml'),
        throwsA(isA<SpecReaderException>()),
      );
    });

    group('empty security requirement (optional auth)', () {
      const specWithEmptySecurity = '''
openapi: 3.1.0
info:
  title: Optional Auth API
  version: 1.0.0
security:
  - {}
  - bearerAuth: []
paths:
  /cupons/validar:
    post:
      operationId: validarCupom
      security:
        - {}
        - bearerAuth: []
      responses:
        '200':
          description: OK
          content:
            application/json:
              schema:
                \$ref: '#/components/schemas/Cupom'
components:
  securitySchemes:
    bearerAuth:
      type: http
      scheme: bearer
  schemas:
    Cupom:
      type: object
      properties:
        codigo:
          type: string
''';

      test('parses v3.1 spec with `- {}` security entries', () {
        final spec = reader.parse(specWithEmptySecurity);

        expect(spec.info.title, 'Optional Auth API');
        final operation = spec.paths['/cupons/validar']?.post;
        expect(operation, isNotNull);
        expect(operation!.operationId, 'validarCupom');
        expect(operation.responses.containsKey('200'), isTrue);
        expect(spec.components?.schemas?.containsKey('Cupom'), isTrue);
      });

      test('keeps the non-empty security requirements', () {
        final spec = reader.parse(specWithEmptySecurity);
        final operation = spec.paths['/cupons/validar']!.post!;

        expect(operation.security, hasLength(1));
        expect(spec.security, hasLength(1));
      });
    });
  });
}
