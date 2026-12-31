<?php

namespace App\Entity;

use ApiPlatform\Metadata\ApiProperty;
use ApiPlatform\Metadata\ApiResource;
use ApiPlatform\Metadata\Get;
use ApiPlatform\Metadata\GetCollection;
use ApiPlatform\Metadata\Post;
use App\Repository\NoteRepository;
use Doctrine\DBAL\Types\Types;
use Doctrine\ORM\Mapping as ORM;
use Symfony\Component\Validator\Constraints as Assert;

/**
 * A note of the start page, also available at /api/notes.
 */
#[ApiResource(
    operations: [new GetCollection(), new Get(), new Post()],
    order: ['id' => 'DESC'],
    paginationItemsPerPage: 20,
)]
#[ORM\Entity(repositoryClass: NoteRepository::class)]
class Note
{
    #[ORM\Id]
    #[ORM\GeneratedValue]
    #[ORM\Column]
    private ?int $id = null;

    #[ORM\Column(type: Types::DATETIME_IMMUTABLE)]
    #[ApiProperty(writable: false)]
    private \DateTimeImmutable $created;

    public function __construct(
        #[ORM\Column(length: 200)]
        #[Assert\NotBlank(normalizer: 'trim')]
        #[Assert\Length(max: 200)]
        private string $text,
    ) {
        $this->created = new \DateTimeImmutable('now', new \DateTimeZone('UTC'));
    }

    public function getId(): ?int
    {
        return $this->id;
    }

    public function getText(): string
    {
        return $this->text;
    }

    public function getCreated(): \DateTimeImmutable
    {
        return $this->created;
    }
}
